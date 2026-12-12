import Foundation
import Observation

/// Earlier versions drew the matrix on the desktop picture. This one no longer does: all that is
/// left is putting back the picture each display had before, wherever ours is still showing.
/// Nothing is ever rendered or set as a new matrix here.
@MainActor
@Observable
public final class WallpaperRestorer {
    public private(set) var lastError: String?

    @ObservationIgnored private let store: AppStore
    @ObservationIgnored private let environment: DisplayEnvironment
    /// Where the earlier versions wrote their renders. A picture from this folder is one of ours.
    @ObservationIgnored private let outputDirectory: URL

    public init(store: AppStore, environment: DisplayEnvironment, outputDirectory: URL) {
        self.store = store
        self.environment = environment
        self.outputDirectory = outputDirectory
    }

    public func displays() -> [DisplayInfo] { environment.displays() }

    /// Call once when the app starts. If the earlier version was still drawing, every display it
    /// drew on is marked to be put back, connected or not, and drawing is switched off for good.
    public func retire() {
        if store.settings.autoApply {
            store.updateSettings { settings in
                for (id, preference) in settings.displays where preference.enabled {
                    settings.restoreOnSight.insert(id)
                }
                settings.autoApply = false
            }
        }
        restoreVisible()
    }

    /// Call when the app starts, when another Space comes into view and when displays change.
    /// A picture set through NSWorkspace only covers the Space that is showing, and a display may
    /// have been unplugged, so marked displays are put back whenever they are seen showing ours.
    public func restoreVisible() {
        lastError = nil
        for display in environment.displays()
        where store.settings.restoreOnSight.contains(display.id) && showsRender(display.id) {
            guard let target = restoreTarget(display.id) else { continue }
            do {
                try environment.setWallpaper(target, for: display.id)
            } catch {
                lastError = "\(display.name): \(error.localizedDescription)"
            }
        }
    }

    /// Connected displays that still show our picture and have nothing to go back to.
    public func stuckDisplays() -> [DisplayInfo] {
        environment.displays().filter { showsRender($0.id) && restoreTarget($0.id) == nil }
    }

    /// The user's own file while it exists, otherwise our copy of it.
    private func restoreTarget(_ id: String) -> URL? {
        let fm = FileManager.default
        if let path = store.settings.originalWallpapers[id], fm.fileExists(atPath: path) { return URL(fileURLWithPath: path) }
        if let path = store.settings.originalBackups[id], fm.fileExists(atPath: path) { return URL(fileURLWithPath: path) }
        return nil
    }

    private func showsRender(_ id: String) -> Bool {
        guard let url = environment.currentWallpaper(for: id) else { return false }
        return url.deletingLastPathComponent().standardizedFileURL.path == outputDirectory.standardizedFileURL.path
    }
}
