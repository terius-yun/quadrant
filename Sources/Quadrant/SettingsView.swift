import SwiftUI
import QuadrantCore

enum WidgetHelp {
    static var invitation: String { L("Add Quadrant as a native Mac widget.") }
    static var howToAdd: String { L("Right-click an empty spot on the desktop → Edit Widgets → search for Quadrant and place it on the display you want.") }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppStore.self) private var store
    @Environment(WallpaperRestorer.self) private var restorer
    @Environment(LockScreenController.self) private var lockScreen
    @State private var stuck: [DisplayInfo] = []
    @State private var displays: [DisplayInfo] = []

    var body: some View {
        Form {
            Section("Language") {
                Picker("Language", selection: Binding(
                    get: { store.settings.language },
                    set: { language in store.updateSettings { $0.language = language } })) {
                    Text("Follow macOS").tag(AppLanguage.system)
                    // Each language is named in itself, whichever language is showing.
                    Text(verbatim: "English").tag(AppLanguage.en)
                    Text(verbatim: "한국어").tag(AppLanguage.ko)
                }
                Text("Widget names in the widget gallery always follow macOS.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Quick Add") {
                ShortcutRecorder()
                Text("Open quick add in the menu bar from anywhere with this shortcut. Press Tab while typing to change the area.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section("Widgets") {
                Text(WidgetHelp.invitation)
                Text(WidgetHelp.howToAdd)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section("Lock Screen") {
                let preference = store.settings.lockScreen
                Toggle("Show to-dos on the lock screen", isOn: Binding(
                    get: { preference.enabled },
                    set: { on in store.updateSettings { $0.lockScreen.enabled = on } }))
                Text("While the screen is locked, the board appears on the chosen display. Anyone can see a locked screen.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Picker("Display", selection: Binding(
                    get: { LockTarget(preference, connected: displays) },
                    set: { target in store.updateSettings { target.apply(to: &$0.lockScreen) } })) {
                    Text("All Displays").tag(LockTarget.all)
                    Text("Main Display").tag(LockTarget.main)
                    ForEach(displays) { display in
                        Text("\(display.name) (\(Int(display.spec.pixelSize.width)) × \(Int(display.spec.pixelSize.height)))")
                            .tag(LockTarget.display(display.id))
                    }
                }
                .disabled(!preference.enabled)
                Picker("Size", selection: Binding(
                    get: { preference.size },
                    set: { size in store.updateSettings { $0.lockScreen.size = size } })) {
                    Text("Small").tag(LockPanelSize.small)
                    Text("Medium").tag(LockPanelSize.medium)
                    Text("Large").tag(LockPanelSize.large)
                }
                .pickerStyle(.segmented)
                .disabled(!preference.enabled)
                if !lockScreen.isAvailable {
                    Text("Lock screen display is not available on this version of macOS")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            .disabled(!lockScreen.isAvailable)

            if !stuck.isEmpty {
                Section("Previous Wallpaper") {
                    ForEach(stuck) { display in
                        StuckDisplayRow(display: display)
                    }
                }
            }

            if restorer.lastError != nil || store.lastSaveError != nil {
                Section {
                    if let error = restorer.lastError {
                        Label("Could not restore the previous wallpaper: \(error)", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                    if let error = store.lastSaveError {
                        Label("Could not save your to-dos: \(error)", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            stuck = restorer.stuckDisplays()
            displays = restorer.displays()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)) { _ in
            stuck = restorer.stuckDisplays()
            displays = restorer.displays()
        }
    }
}

/// The choices in the lock screen's display picker.
enum LockTarget: Hashable {
    case all, main, display(String)

    /// A chosen display that is not connected right now shows as the main one, which is where
    /// the board goes meanwhile. The choice itself is kept until the user picks something else.
    init(_ preference: LockScreenPreference, connected: [DisplayInfo]) {
        if preference.allDisplays {
            self = .all
        } else if let id = preference.displayID, connected.contains(where: { $0.id == id }) {
            self = .display(id)
        } else {
            self = .main
        }
    }

    func apply(to preference: inout LockScreenPreference) {
        switch self {
        case .all: preference.allDisplays = true
        case .main: preference.allDisplays = false; preference.displayID = nil
        case .display(let id): preference.allDisplays = false; preference.displayID = id
        }
    }
}

/// A display that still shows the matrix an earlier version drew, with nothing to put back.
struct StuckDisplayRow: View {
    let display: DisplayInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(display.name)
            HStack(alignment: .firstTextBaseline) {
                Text("This display still shows a board wallpaper drawn by an earlier version. The previous wallpaper file is gone, so it cannot be restored.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button("Choose in System Settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Wallpaper-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .font(.caption)
            }
        }
    }
}

/// Shown once, on first launch: how to put the widget on the desktop.
struct OnboardingView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("See Your To-Dos in Widgets").font(.title2.weight(.semibold))
            Text("When you edit to-dos in this app or the menu bar, the Quadrant widgets on your desktop follow. Click ○ on a widget to complete that to-do.")
                .fixedSize(horizontal: false, vertical: true)
            Text(WidgetHelp.invitation)
            Text(WidgetHelp.howToAdd)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("OK") { store.updateSettings { $0.didOnboard = true } }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
    }
}
