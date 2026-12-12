import SwiftUI
import QuadrantCore

/// Quick add: type a short to-do, pick its quadrant, add. Shown under the menu bar icon, by a
/// click on it or by the global shortcut.
struct QuickAddView: View {
    /// Closes the popover this is shown in.
    var close: () -> Void = {}

    @Environment(AppModel.self) private var model
    @Environment(AppStore.self) private var store
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings
    @State private var text = ""
    @State private var justAdded = false
    @FocusState private var fieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("New to-do", text: $text)
                .textFieldStyle(.roundedBorder)
                .focused($fieldFocused)
                .onSubmit(add)
                // Tab steps through the quadrants, Shift-Tab goes back. There is nowhere else for
                // Tab to go while typing: the quadrant is the only other thing to choose.
                .onKeyPress(keys: [.tab, KeyEquivalent("\u{19}")]) { press in
                    let back = press.modifiers.contains(.shift) || press.key == KeyEquivalent("\u{19}")
                    model.quickAddQuadrant = back ? model.quickAddQuadrant.previous : model.quickAddQuadrant.next
                    return .handled
                }

            Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                GridRow {
                    quadrantButton(.tackleFirst)
                    quadrantButton(.planAhead)
                }
                GridRow {
                    quadrantButton(.respondAsNeeded)
                    quadrantButton(.doLater)
                }
            }

            HStack {
                if justAdded {
                    Label("Added to \(model.quickAddQuadrant.title)", systemImage: "checkmark")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Press Tab to change area")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Add", action: add)
                    .keyboardShortcut(.defaultAction)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            Divider()

            HStack {
                Button("Open Board", action: openBoard)
                Button("Settings…", action: showSettings)
                Spacer()
                if model.quickAddShortcutWorks {
                    Text(store.settings.quickAddShortcut.display)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .help("Open quick add from anywhere with this shortcut")
                }
            }
        }
        .padding(12)
        .frame(width: 320)
        .onAppear { fieldFocused = true }
    }

    private func openBoard() {
        close()
        openWindow(id: "board")
        NSApp.activate(ignoringOtherApps: true)
    }

    private func showSettings() {
        close()
        openSettings()
        NSApp.activate(ignoringOtherApps: true)
    }

    private func quadrantButton(_ quadrant: Quadrant) -> some View {
        let selected = model.quickAddQuadrant == quadrant
        return Button {
            model.quickAddQuadrant = quadrant
            fieldFocused = true
        } label: {
            Text(quadrant.title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.title(quadrant).color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(Palette.fill(quadrant).color, in: RoundedRectangle(cornerRadius: 6))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Palette.title(quadrant).color, lineWidth: selected ? 2 : 0)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func add() {
        guard store.add(text, to: model.quickAddQuadrant) != nil else { return }
        text = ""
        fieldFocused = true
        justAdded = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            justAdded = false
        }
    }
}
