import AppKit

/// Verification aid, off unless `QUADRANT_SNAPSHOT_DIR` is set: on SIGUSR1 the app writes a PNG of
/// each of its own visible windows into that folder, and on SIGUSR2 it opens or closes the
/// quick add as the global shortcut would. Lets the UI be checked without screen recording.
@MainActor
enum DebugSnapshot {
    private static var source: DispatchSourceSignal?
    private static var toggleSource: DispatchSourceSignal?

    static func installIfRequested() {
        guard let path = ProcessInfo.processInfo.environment["QUADRANT_SNAPSHOT_DIR"], !path.isEmpty else { return }
        let directory = URL(fileURLWithPath: path, isDirectory: true)
        signal(SIGUSR1, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
        source.setEventHandler { MainActor.assumeIsolated { capture(to: directory) } }
        source.resume()
        self.source = source

        // SIGUSR2 stands in for the global shortcut, which a script cannot press.
        signal(SIGUSR2, SIG_IGN)
        let toggle = DispatchSource.makeSignalSource(signal: SIGUSR2, queue: .main)
        toggle.setEventHandler { MainActor.assumeIsolated { AppModel.shared.toggleQuickAdd() } }
        toggle.resume()
        toggleSource = toggle
    }

    private static func capture(to directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for (index, window) in NSApp.windows.enumerated() where window.isVisible {
            guard let view = window.contentView?.superview ?? window.contentView,
                  let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { continue }
            view.cacheDisplay(in: view.bounds, to: bitmap)
            let title = window.title.isEmpty ? "untitled" : window.title.replacingOccurrences(of: "/", with: "-")
            try? bitmap.representation(using: .png, properties: [:])?
                .write(to: directory.appendingPathComponent("window-\(index)-\(title).png"))
        }
    }
}
