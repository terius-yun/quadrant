import SwiftUI
import QuadrantCore

@main
enum Main {
    /// Kept for as long as the app runs: only one copy may use the data folder.
    private static var instanceLock: InstanceLock?

    static func main() {
        let arguments = CommandLine.arguments
        if let flag = arguments.firstIndex(of: "--render-preview"), flag + 1 < arguments.count {
            MainActor.assumeIsolated { PreviewCommand.run(outputPath: arguments[flag + 1]) }
            return
        }
        guard let lock = InstanceLock(directory: StateFile.defaultDirectory) else {
            // Another copy already has this data folder. Two copies would each save their own
            // board over the other's, so bring that one forward and stop here.
            let identifier = Bundle.main.bundleIdentifier ?? "app.quadrant.Quadrant"
            NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
                .first { $0 != .current }?.activate()
            fputs("Quadrant is already running with this data folder.\n", stderr)
            return
        }
        instanceLock = lock
        QuadrantApp.main()
    }
}

struct QuadrantApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    private let model = AppModel.shared

    var body: some Scene {
        Window("Quadrant", id: "board") {
            BoardView()
                .followingLanguage(of: model.store)
                .environment(model)
                .environment(model.store)
                .environment(model.restorer)
        }
        .defaultSize(width: 1100, height: 720)
        // A tap on a widget arrives as quadrant://board and opens (or brings forward) this window.
        .handlesExternalEvents(matching: ["board"])

        Settings {
            SettingsView()
                .followingLanguage(of: model.store)
                .environment(model)
                .environment(model.store)
                .environment(model.restorer)
                .environment(model.lockScreen)
        }
    }
}

/// Owns the store and everything that follows it: the widgets and what is left of the wallpaper.
@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    let store: AppStore
    let restorer: WallpaperRestorer
    let lockScreen: LockScreenController
    /// The quadrant last picked in the menu bar, remembered while the app runs.
    var quickAddQuadrant: Quadrant = .tackleFirst

    /// False when the global shortcut could not be claimed (another app has it).
    private(set) var quickAddShortcutWorks = false

    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var menuBarItem: MenuBarItem?
    @ObservationIgnored private var hotKey: HotKey?

    private init() {
        let directory = StateFile.defaultDirectory
        store = AppStore(file: StateFile(directory: directory))
        restorer = WallpaperRestorer(
            store: store,
            environment: SystemDisplayEnvironment(),
            outputDirectory: directory.appendingPathComponent("Wallpapers", isDirectory: true))
        lockScreen = LockScreenController(store: store)
    }

    /// What the global shortcut does: exactly what a click on the menu bar icon does.
    func toggleQuickAdd() { menuBarItem?.toggle() }

    /// Changes the shortcut. If the system refuses the new one, the old one stays in place.
    @discardableResult
    func setQuickAddShortcut(_ shortcut: KeyShortcut) -> Bool {
        guard shortcut.isValid, hotKey?.register(shortcut) == true else {
            resumeQuickAddShortcut()
            return false
        }
        store.updateSettings { $0.quickAddShortcut = shortcut }
        quickAddShortcutWorks = true
        return true
    }

    func suspendQuickAddShortcut() { hotKey?.unregister() }

    func resumeQuickAddShortcut() {
        quickAddShortcutWorks = hotKey?.register(store.settings.quickAddShortcut) ?? false
    }

    /// Called once the app has launched.
    func start() {
        let restorer = restorer, lockScreen = lockScreen
        Localization.language = store.settings.language
        store.onChange = { [store] in
            Localization.language = store.settings.language
            WidgetBridge.boardChanged()
            lockScreen.settingsChanged()
        }
        lockScreen.start()

        menuBarItem = MenuBarItem(model: self)
        hotKey = HotKey { [weak self] in self?.toggleQuickAdd() }
        resumeQuickAddShortcut()
        // The widgets read the data file directly, so there must be one even before the first to-do.
        store.writeIfMissing()
        WidgetBridge.boardChanged()
        WidgetBridge.startListening(store: store)

        // Earlier versions drew the matrix on the desktop picture: put the previous pictures back.
        restorer.retire()
        // A picture set through NSWorkspace only covers the Space that is showing, so the other
        // Spaces (and displays that were unplugged) are put back as they come into view.
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { restorer.restoreVisible() }
            })
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { restorer.restoreVisible() }
            })
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        AppModel.shared.start()
        DebugSnapshot.installIfRequested()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls { WidgetBridge.handle(url, store: AppModel.shared.store) }
    }

    func applicationWillTerminate(_ notification: Notification) {
        WidgetBridge.flush()
    }

    /// The app keeps running in the menu bar after its window is closed.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

/// `Quadrant --render-preview <dir>`: writes, for every connected display, the board as it would
/// appear on that display's lock screen (medium size). A way to look at it without locking.
@MainActor
enum PreviewCommand {
    static func run(outputPath: String) {
        let store = AppStore(file: StateFile(directory: StateFile.defaultDirectory))
        let directory = URL(fileURLWithPath: outputPath, isDirectory: true)
        for display in SystemDisplayEnvironment().displays() {
            let scale = display.spec.scale
            let points = CGSize(width: display.spec.pixelSize.width / scale, height: display.spec.pixelSize.height / scale)
            let frame = LockScreenLayout.panelFrame(in: points, size: store.settings.lockScreen.size)
            let name = display.name.map { $0.isLetter || $0.isNumber ? $0 : "-" }
            let url = directory.appendingPathComponent("\(String(name)).png")
            let image = WallpaperRenderer.renderPanel(
                board: store.board, pixelSize: CGSize(width: frame.width * scale, height: frame.height * scale), scale: scale)
            do {
                try WallpaperRenderer.writePNG(image, to: url)
                print("\(url.path)  \(image.width)x\(image.height)")
            } catch {
                print("failed \(url.path): \(error.localizedDescription)")
            }
        }
    }
}

extension View {
    /// Shows this view's text in the language chosen in Settings, and rebuilds it when that changes
    /// (some of the text is plain strings that would otherwise keep the old language).
    func followingLanguage(of store: AppStore) -> some View {
        environment(\.locale, store.settings.language.locale).id(store.settings.language)
    }
}
