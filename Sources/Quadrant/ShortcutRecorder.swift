import AppKit
import QuadrantCore
import SwiftUI

/// Shows the quick-add shortcut and lets the user press a new one.
struct ShortcutRecorder: View {
    @Environment(AppModel.self) private var model
    @Environment(AppStore.self) private var store
    @State private var recording = false
    @State private var message: String?
    @State private var monitor: Any?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent("Shortcut") {
                HStack {
                    Button(recording ? L("Press the new shortcut…") : store.settings.quickAddShortcut.display) {
                        recording ? stop() : start()
                    }
                    .frame(minWidth: 150)
                    if store.settings.quickAddShortcut != .quickAddDefault, !recording {
                        Button("Default") { apply(.quickAddDefault) }
                    }
                }
            }
            Text(recording ? L("Press Esc to cancel.") : L("Click the button, then press the key combination you want."))
                .font(.caption)
                .foregroundStyle(.secondary)
            if let message {
                Text(message).font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            } else if !model.quickAddShortcutWorks, !recording {
                Text("Another app is using this shortcut, so it could not be registered. Choose a different combination.")
                    .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }
        }
        .onDisappear(perform: stop)
    }

    private func start() {
        message = nil
        recording = true
        // The current shortcut is let go of while recording, or pressing it again would open quick add.
        model.suspendQuickAddShortcut()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            MainActor.assumeIsolated { pressed(event) }
            return nil
        }
    }

    private func stop() {
        guard recording else { return }
        recording = false
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        model.resumeQuickAddShortcut()
    }

    private func pressed(_ event: NSEvent) {
        if event.keyCode == 53 { stop(); return }   // Esc
        guard let shortcut = KeyLabel.shortcut(from: event) else { return }
        guard shortcut.isValid else {
            message = L("Hold at least one of ⌘, ⌃ or ⌥.")
            return
        }
        stop()
        apply(shortcut)
    }

    private func apply(_ shortcut: KeyShortcut) {
        message = model.setQuickAddShortcut(shortcut)
            ? nil
            : L("\(shortcut.display) is in use by another app and could not be registered. The previous shortcut stays.")
    }
}
