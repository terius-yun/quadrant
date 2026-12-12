import SwiftUI
import UniformTypeIdentifiers
import QuadrantCore

/// One cell: its title, its to-dos, and a field to add another.
struct QuadrantCellView: View {
    let quadrant: Quadrant

    @Environment(AppStore.self) private var store
    @State private var draft = ""
    @State private var isDropTarget = false
    @FocusState private var addFieldFocused: Bool

    var body: some View {
        let items = store.board.active(in: quadrant)
        VStack(alignment: .leading, spacing: 8) {
            Text(quadrant.title)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Palette.title(quadrant).color)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(items) { item in
                        TodoRowView(item: item)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.title(quadrant).color.opacity(0.7))
                TextField("Add a to-do", text: $draft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.itemText.color)
                    .focused($addFieldFocused)
                    .onSubmit(add)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 6))
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Palette.fill(quadrant).color)
        .overlay {
            if isDropTarget {
                Rectangle().strokeBorder(Palette.title(quadrant).color.opacity(0.6), lineWidth: 2)
            }
        }
        // Dropping on the empty part of a cell sends the item to the bottom of it.
        .onDrop(of: [.plainText], delegate: TodoDropDelegate(
            onEnter: { _ in isDropTarget = true },
            onExit: { isDropTarget = false },
            onDrop: { id, _ in store.move(id, to: quadrant, at: .max) }))
    }

    private func add() {
        if store.add(draft, to: quadrant) != nil { draft = "" }
        addFieldFocused = true
    }
}

/// Accepts a dragged to-do (its id travels as plain text) and reports where over the view it is.
struct TodoDropDelegate: DropDelegate {
    /// A dragged to-do has come over the view.
    var onEnter: (CGPoint) -> Void
    /// It moved while over the view.
    var onMove: (CGPoint) -> Void = { _ in }
    /// It left, or was dropped.
    var onExit: () -> Void
    var onDrop: (UUID, CGPoint) -> Void

    func validateDrop(info: DropInfo) -> Bool { info.hasItemsConforming(to: [.plainText]) }

    func dropEntered(info: DropInfo) { onEnter(info.location) }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        // Only ever refines a hover that dropEntered started: one more update can arrive after
        // the drop itself, and it must not bring the highlight back.
        onMove(info.location)
        return DropProposal(operation: .move)
    }

    func dropExited(info: DropInfo) { onExit() }

    func performDrop(info: DropInfo) -> Bool {
        onExit()
        guard let provider = info.itemProviders(for: [.plainText]).first else { return false }
        let location = info.location
        let onDrop = onDrop
        _ = provider.loadObject(ofClass: NSString.self) { object, _ in
            // Text dragged in from elsewhere is not a to-do id and is ignored.
            guard let text = object as? String, let id = UUID(uuidString: text) else { return }
            Task { @MainActor in onDrop(id, location) }
        }
        return true
    }
}
